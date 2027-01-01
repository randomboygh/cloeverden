extends "res://src/client/input/pilot/pilot_body.gd"
## The seventh part of the autopilot: the first home. The simplest ready blueprint of a home (Blueprints: the fewest blocks,
## open from the start) is laid as a ghost near the camp, its blocks are made a few at a time and set one by one.

const Blueprints := preload("res://src/shared/content/blueprints.gd")

## Blocks carried to the site at once, and how far from the camp the site may be, cells.
const LOAD := 6
const SITE_FAR := 26
## How near its place by the wall the body comes, cells.
const STANDS := 0.7

## The site of the house: its lowest corner, null for none laid; whether it was looked for in vain, or the house stands.
var _site: Variant = null
var _house_done := false


## Works at the house: "have" once it stands.
func _house() -> String:
	if _house_done or Tools.best_of(game.character.inventory, "axe") == "":
		return "have"
	if _site == null:
		return _lay_house()
	var ghost := _ghosts()
	if ghost.is_empty():
		_house_done = true
		_glad()
		return "have"
	ghost = ghost.filter(func(g: Array) -> bool: return not _left_alone(g[0]))
	if ghost.is_empty():
		return "no"
	var item: String = _canon(ghost[0][1])
	var left := ghost.filter(func(g: Array) -> bool: return _canon(g[1]) == item).size()
	if _has(item) < mini(LOAD, left):
		return _get_thing(item, mini(LOAD, left))
	var by := _stand_by(ghost[0][0])
	_take_up({"what": "build", "item": item, "cell": ghost[0][0], "at": by + HANDS_UP, "key": Vector3i((by / CELL).round()), "left": _ghosts().size()})
	return "busy"


## Where to stand to build cell `c`: on the ground two cells off the house, the nearest to it (a body by the walls is in
## their way), the cell itself where there is no such ground.
func _stand_by(c: Vector3i) -> Vector3:
	var best := _middle(c)
	var best_way := INF
	for x in range(_site_rect.position.x, _site_rect.end.x):
		for z in range(_site_rect.position.y, _site_rect.end.y):
			if _site_rect.grow(-1).has_point(Vector2i(x, z)):
				continue
			var y: int = game.world.surface_y(x, z)
			var at := _top_of(Vector3i(x, y - 1, z))
			var way := _flat(at, _middle(c)) + _flat(at, _feet()) * 0.1
			if absi(y - _site.y) <= 1 and way < best_way and not _trees().has(Vector2i(x, z)) and not _left_alone(Vector3i((at / CELL).round())):
				best_way = way
				best = at
	return best


## The ghost cells of the site, the lowest first, then the nearest: [cell, item].
func _ghosts() -> Array:
	var out := []
	for c: Vector3i in game.plans.cells:
		if maxi(absi(c.x - _site.x), absi(c.z - _site.z)) < 16 and Items.has(str(game.plans.cells[c])):
			out.append([c, str(game.plans.cells[c])])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0].y < b[0].y or a[0].y == b[0].y and _flat(_middle(a[0]), _feet()) < _flat(_middle(b[0]), _feet()))
	return out


func _lay_house() -> String:
	var plan := {}
	for r: Dictionary in Blueprints.of_kind("home"):
		if int(r.level) == 0 and Blueprints.possible(r) and (plan.is_empty() or r.size[0] * r.size[2] < plan.size[0] * plan.size[2]):
			plan = r
	if plan.is_empty() or not _camp.is_finite():
		return "no"
	var n: int = maxi(plan.size[0], plan.size[2]) + 1
	var mid := Vector2i(floori(_camp.x / CELL), floori(_camp.z / CELL))
	for ring in range(6, SITE_FAR):
		for i in range(0, 8 * ring, 3):
			var col := mid + WorkField.ring_col(ring, i)
			var y := _level_ground(col, n)
			if y > 0:
				_site = Vector3i(col.x, y, col.y)
				_site_rect = Rect2i(col, Vector2i(plan.size[0], plan.size[2])).grow(2)
				_tell("[pilot_plans]")
				game.net.request(Protocol.PLAN_BLUEPRINT, [_site, plan.id, 0, false, 1, {}, false, false]).then(func(v: Variant) -> void:
					Journal.info("game", "autopilot: blueprint %s at %s: %s" % [plan.id, _site, v], true)
					if not v is int or v <= 0:
						_site = null
						_site_rect = Rect2i()
						_house_done = true)
				_wait = 1.5
				return "busy"
	return "no"


func _planned() -> Dictionary:
	return game.plans.cells


## Builds the ghost cells within reach one after another while the bag has blocks.
func _run_build(delta: float) -> void:
	if not _go(_job.at, STANDS * CELL, Vector3i((_job.at / CELL).floor()), delta):
		return
	if not _planned().has(_job.cell) or _has(_job.item) == 0:
		_done(0.1)
		return
	_face(_middle(_job.cell))
	if not _able("place") or game.controls.cooldown > 0.0:
		return
	if _ghosts().size() < _job.left:
		_job.left = _ghosts().size()
		_vain = 0
	else:
		_vain += 1
	if _vain > VAIN:
		_leave_alone(_job.cell)
		_give_up("it is not built")
		return
	game.controls.build_step()
	game.controls.cooldown = maxf(game.controls.cooldown, 0.4)
