extends "res://src/client/input/work/work_haul.gd"
## The third part of the lock on the action button (WorkLock): digging. Ore is taken layer by layer: all of a vein that
## shows first, then what that laid bare. Stone, clay, sand and earth (the quarry, the setting `work_quarry`) are taken off
## a square of ground (`site`) and leave it even, layer by layer: begun in a slope, all of it that stands over the feet;
## begun in the ground, DEEP levels under them too; begun under a roof, a hall as high as a body needs. What grows, stands
## or is built there is not dug under, no water is let in and no cave opened. Out of a pit a way on foot is left: steps.

const Mat := preload("res://src/shared/content/materials.gd")
const Body := preload("res://src/shared/game/player/body.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")

## How near the middle of the body comes to where it would be, out of the pit, cells.
const BY_EDGE := 1.0
## The quarry: this many columns to each side of the cell struck first, this many levels up from the feet and down from
## them, and as many up under a roof.
const HALF := 5
const RISES := 8
const DEEP := 8
const HALL := 3
## What is dug after the rest of its layer weighs as more cells of way than there are across the quarry.
const LAST := 64.0
## What the work gives is picked up this many cells round a vein, and round the middle of a quarry.
const VEIN_FAR := float(WorkSearch.VEIN) + 3.0
const SITE_FAR := HALF * 1.5 + 1.0

## The vein worked: its first cell, the level dug now, the level the body stood at beside it (it must be able to climb back
## there), the ore whose digging would have shut it in the pit (tried once more at the end of its level), and whether
## the ore round the body was looked over since the last one was dug. All but the first and the last are the quarry's too.
var _vein := Vector3i.ZERO
var _level := 0
var _top := 0
var _steps := {}
var _looked := false
## The quarry's columns (no area for any other work), the level of the cells the feet were in as it began, the highest and
## the lowest level dug now, whether it goes in under what stands over it, the class of the tool it was begun with, and the
## side of it its steps go along (a unit across the ground).
var site := Rect2i()
## Its edge as the cursor marks it (Cursor.show_site), and whether one shows whatever the lock does (hold_rim).
var rim: Array = []
var rim_held := false
var _floor := 0
var _high := 0
var _low := 0
var _hall := false
var _with := ""
var _side := Vector2i.UP
## From this level up the body cannot come near its cells: they are dug from afar.
var _afar := 0
## What is left of the quarry's layer to dig, and where the way out of the pit was found to end last.
var _left: Array[Vector3i] = []
var _exit := Vector3i.ZERO


# --- Ore ----------------------------------------------------------------------------------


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
	site = Rect2i()
	_vein = cell
	_litter = Vector2i(cell.x, cell.z)
	_litter_far = VEIN_FAR
	_level = cell.y
	_top = _foothold().y
	_steps = {}


func _look_round() -> void:
	_looked = true
	search.look_for_ore()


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


# --- The quarry ---------------------------------------------------------------------------


## Lays the quarry round `cell`, struck first. False when there is nothing of it to dig.
func _begin_quarry(cell: Vector3i) -> bool:
	site = Rect2i(cell.x - HALF, cell.z - HALF, 2 * HALF + 1, 2 * HALF + 1)
	_litter = Vector2i(cell.x, cell.z)
	_litter_far = SITE_FAR
	_claim = _claim_at(cell)
	_floor = _foothold().y
	_top = _floor
	_high = _floor + RISES - 1
	_low = _floor if cell.y >= _floor else mini(cell.y, _floor - 1) - DEEP + 1
	_hall = _covered(cell)
	_with = game.controls.tool_record().tool
	_afar = _high + 1
	_steps = {}
	_left = []
	# Its steps are at the side the view shows whole: the far one.
	var up := PixelView.world_dir(Vector2.UP)
	_side = Vector2i(signi(roundi(up.x * 2.0)), 0) if absf(up.x) > absf(up.y) else Vector2i(0, signi(roundi(up.y * 2.0)))
	var first: Variant = _ground()
	if first == null:
		site = Rect2i()
		return false
	_level = _layer(first)
	_trace_rim()
	return true


## The cells round the quarry, for its edge to be marked on (`rim`): the ground's, seen from the level the body stands at.
func _trace_rim() -> void:
	rim = []
	for s: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		for i in 2 * HALF + 1:
			var x := site.position.x + i if s.x == 0 else site.position.x - 1 if s.x > 0 else site.end.x
			var z := site.position.y + i if s.y == 0 else site.position.y - 1 if s.y > 0 else site.end.y
			var y := _floor + (HALL if _hall else RISES) - 1
			var m: int = game.world.get_cell(x, y, z)
			if _stands(m) and m != Mat.LOG:
				# (A wall goes up there: the mark is at its foot.)
				y = _floor - 1
			while y > _floor - DEEP and (m == Mat.LOG or not _stands(m)):
				y -= 1
				m = game.world.get_cell(x, y, z)
			rim.append([Vector3i(x, y, z), s, i == 0 or i == 2 * HALF])


## Marks the edge a quarry dug where the body stands would have, though none is (the benchmark, Hud.hold_lock).
func hold_rim(held: bool) -> void:
	rim_held = held
	if not held or on:
		return
	var foot := _foothold()
	site = Rect2i(foot.x - HALF, foot.z - HALF, 2 * HALF + 1, 2 * HALF + 1)
	_floor = foot.y
	_hall = false
	_trace_rim()
	site = Rect2i()


## The next cell of the quarry; between two layers what lies about is picked up (but for what lies on one the body cannot
## come up to: that comes down with it). Dug out, the body climbs out of it and the lock opens.
func _next_ground() -> void:
	var cell: Variant = _ground()
	if (cell == null or _layer(cell) != _level) and _level < _afar and _takes_up():
		return
	if cell == null:
		_job = _way_out()
		if _job.is_empty():
			open("[lock_quarry_done]")
		return
	_level = _layer(cell)
	_from_afar = cell.y >= _afar
	_job = {"what": "ground", "cell": cell, "at": _middle(cell)}


## The cell of the quarry dug next, null for none left: of its highest layer the nearest to the body, the steps after the
## rest of it and what is under the feet last of all.
func _ground() -> Variant:
	var w = game.world
	var from: Vector3 = game.player.position / CELL
	while true:
		if _left.is_empty():
			_look_over()
		if _left.is_empty():
			return null
		var best := -1
		var best_way := INF
		for i in _left.size():
			var c := _left[i]
			var way := Vector2(c.x + 0.5 - from.x, c.z + 0.5 - from.z).length()
			if way < WorkSearch.UNDER_FEET and c.y < from.y:
				way += LAST * 2.0
			elif _steps.has(c) or _is_step(c):
				way += LAST
			if way < best_way:
				best_way = way
				best = i
		var cell := _left[best]
		if not _skip.has(cell) and _stands(w.get_cell(cell.x, cell.y, cell.z)):
			if _ground_fits(cell):
				return cell
			_skip[cell] = true
		_left.remove_at(best)
	return null


## Looks the quarry's columns over for the highest layer there is (_left).
func _look_over() -> void:
	var layer := -1
	var top := -1
	for x in range(site.position.x, site.end.x):
		for z in range(site.position.y, site.end.y):
			var y := _column(x, z)
			var c := Vector3i(x, y, z)
			if y < 0 or _layer(c) < layer:
				continue
			if _layer(c) > layer:
				layer = _layer(c)
				_left.clear()
			top = maxi(top, y)
			_left.append(c)
	# (Nothing stands over that, so it is not looked over again; but a hall's walls are laid bare one by one.)
	_high = maxi(top, _floor + HALL - 1) if layer == _floor and _hall else top


## The level of the cell of column x, z dug next, the highest with nothing over it; -1 for none. In a hall a column with
## something over it gives its wall, where a side of it lies bare.
func _column(x: int, z: int) -> int:
	var w = game.world
	var y := _high
	var shut := _stands(w.get_cell(x, y + 1, z))
	while not shut and y >= maxi(_low, _floor + HALL):
		if _stands(w.get_cell(x, y, z)):
			if not _skip.has(Vector3i(x, y, z)):
				return y
			shut = true
		y -= 1
	if shut and not _hall:
		return -1
	y = mini(_high, _floor + HALL - 1)
	while y >= _low:
		var m: int = w.get_cell(x, y, z)
		if m == Mat.WATER:
			return -1
		if _stands(m):
			var c := Vector3i(x, y, z)
			return -1 if _skip.has(c) or shut and y >= _floor and not WorkSearch.bare(w, c) else y
		y -= 1
	return -1


## The layer cell `c` is dug with: its level, and all of a hall's height one.
func _layer(c: Vector3i) -> int:
	return _floor if _hall and c.y >= _floor and c.y < _floor + HALL else c.y


## Whether a cell of material `m` keeps the one under it from being dug from above: any but leaves.
static func _stands(m: int) -> bool:
	return Mat.is_solid(m) and m != Mat.LEAVES


## Whether something stands over `cell` that the quarry leaves: rock higher than it takes, a roof. (Trees do not count.)
func _covered(cell: Vector3i) -> bool:
	var w = game.world
	for y in range(maxi(cell.y + 1, _floor + HALL), w.size_y):
		var m: int = w.get_cell(cell.x, y, cell.z)
		if _stands(m) and m != Mat.LOG and (y > _high or not w.is_natural(cell.x, y, cell.z)):
			return true
	return false


## Whether `c` is one of the steps planned: along the far side of the quarry, each a level lower than the last. (They are
## only dug after the rest of their layer; whether one is left is up to _leaves_a_way.)
func _is_step(c: Vector3i) -> bool:
	var to := Vector2i(c.x, c.z) - site.position
	var across := to.x if _side.x != 0 else to.y
	var along := to.y if _side.x != 0 else to.x
	return across == (2 * HALF if _side.x + _side.y > 0 else 0) and c.y < _floor - 1 - along


## Whether `c` is ground the quarry takes: natural, for the tool it was begun with (a pickaxe digs all, a shovel and bare
## hands down to the rock), with nothing on it that would be lost, and no water or cave to be opened by it.
func _ground_fits(c: Vector3i) -> bool:
	var w = game.world
	var acts = game.actions
	var m: int = w.get_cell(c.x, c.y, c.z)
	var up := c + Vector3i.UP
	if not w.is_natural(c.x, c.y, c.z) or m == Mat.LOG or Mat.is_laid(m) or Mat.is_bed(m) or w.bushes.has(up) \
			or w.ladders.has(up) or w.blocker_top(up.x, up.y, up.z) > 0.0 or not game.placed.at(up).is_empty() \
			or w.trees.has(Vector2i(c.x, c.z)) and w.surface_y(c.x, c.z) == up.y:
		return false
	var t := _tool("pickaxe" if _with == "pickaxe" else "shovel")
	if not acts.works(t, c) or _with != "pickaxe" and Mat.RECORDS[m].dig == "pickaxe":
		return false
	if not _round_home(c) or not _mine(c, "build") or not _firm(c):
		return false
	var fills: Variant = acts.flood_cells(c)
	return fills != null and fills.is_empty()


## Whether no cave is opened with `c` dug out: there is ground under it, and no hollow at a side of it (a hall, itself
## under the ground, may meet one there).
func _firm(c: Vector3i) -> bool:
	var w = game.world
	if not Mat.is_solid(w.get_cell(c.x, c.y - 1, c.z)):
		return false
	for s in range(1, 1 if _hall else 5):
		var n: Vector3i = c + WorkSearch.SIDES[s]
		if not Mat.is_solid(w.get_cell(n.x, n.y, n.z)) and w.surface_y(n.x, n.z) > n.y:
			return false
	return true


## Whether the hand holds what digs `cell`, taking it out of the bag when it does not (AutoTool): a pickaxe where one was
## begun with, a shovel or bare hands else.
func _digs(cell: Vector3i) -> bool:
	if _with == "pickaxe":
		return _takes(cell, "pickaxe")
	var c = game.controls
	if not game.actions.works(c.tool_record(), cell):
		c.auto_tool.for_cell(cell)
	return game.actions.works(c.tool_record(), cell)


## The side of `cell` that lies bare, its top before the others.
func _bare_side(cell: Vector3i) -> Vector3i:
	for s in WorkSearch.SIDES:
		var n := cell + s
		if not Mat.is_solid(game.world.get_cell(n.x, n.y, n.z)):
			return s
	return Vector3i.UP


## Digs `cell` through `face`, but for one whose digging would shut the body in the pit: that is left as a step, tried once
## more at the end of its layer.
func _dig(cell: Vector3i, face: Vector3i) -> void:
	if _leaves_a_way(cell, face):
		game.controls.dig_at(cell, face)
		return
	(_skip if _steps.has(cell) else _steps)[cell] = true
	_job = {}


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


## The way up out of the pit the work left, to the nearest place as high as the body stood before it, {} when it is there
## already or no way leads higher.
func _way_out() -> Dictionary:
	if _stands_at() >= _top:
		return {}
	var out := WorkSearch.climbs_to(game.world, _foothold(), _top, [])
	if out.y <= _stands_at() or _skip.has(out):
		return {}
	# The body's middle as it stands there (TapWalk measures from it).
	var at := (Vector3(out) + Vector3(0.5, 0.0, 0.5)) * CELL + BODY_MIDDLE
	# (The brink of a pit in wild ground is a slope: there the body stands lower than its cell's top, and is out all the same.)
	if (game.player.position + BODY_MIDDLE).distance_to(at) <= BY_EDGE * CELL:
		return {}
	return {"what": "out", "cell": out, "at": at}


## Whether the pit can still be climbed out of with `cell` dug through `face`, or as high as it can now, both from where
## the body stands and from where the cell is (the body goes there for what it gave): else it is left as a step.
func _leaves_a_way(cell: Vector3i, face: Vector3i) -> bool:
	# (The cells the server digs with this blow: of those round `cell` as many as the tool takes and can dig.)
	var gone: Array = game.actions.dig_targets(game.character, Tools.area_cells(cell, face), game.controls.tool_record())
	var out := 1 if site.has_area() else _top
	for from: Vector3i in [_foothold(), cell + Vector3i.UP]:
		var then := _climbs(from, gone)
		if then < out and then < _climbs(from, []):
			return false
	return true


## How high a body standing in cell `from` climbs with the cells `gone` dug out, _top at the most; of the quarry, whether it
## gets out of it (1 or 0).
func _climbs(from: Vector3i, gone: Array) -> int:
	if not site.has_area():
		return WorkSearch.climbs_to(game.world, from, _top, gone).y
	var to := WorkSearch.climbs_to(game.world, from, game.world.size_y, gone, site, _exit)
	if site.has_point(Vector2i(to.x, to.z)):
		return 0
	_exit = to
	return 1
