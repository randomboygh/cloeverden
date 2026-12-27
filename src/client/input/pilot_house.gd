extends "res://src/client/input/pilot_body.gd"
## The sixth part of the autopilot: the first home. The simplest ready blueprint of a home (Blueprints: the fewest blocks,
## open from the start) is laid as a ghost near the camp, its blocks are made a few at a time and set one by one.

const Blueprints := preload("res://src/shared/content/blueprints.gd")

## Blocks carried to the site at once, and how far from the camp the site may be, cells.
const LOAD := 6
const SITE_FAR := 26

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
	var item: String = _canon(ghost[0][1])
	var left := ghost.filter(func(g: Array) -> bool: return _canon(g[1]) == item).size()
	if _has(item) < mini(LOAD, left):
		return _get_thing(item, mini(LOAD, left))
	_take_up({"what": "build", "item": item, "cell": ghost[0][0], "at": _middle(ghost[0][0]), "left": ghost.size()})
	return "busy"


## The ghost cells of the site, the lowest first, then the nearest: [cell, item].
func _ghosts() -> Array:
	var out := []
	for c: Vector3i in game.plans.cells:
		if maxi(absi(c.x - _site.x), absi(c.z - _site.z)) < 16 and Items.has(str(game.plans.cells[c])) and not _left_alone(c):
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
				_tell("[pilot_plans]")
				game.net.request(Protocol.PLAN_BLUEPRINT, [_site, plan.id, 0, false, 1, {}, false, false]).then(func(v: Variant) -> void:
					Journal.info("game", "autopilot: blueprint %s at %s: %s" % [plan.id, _site, v], true)
					if not v is int or v <= 0:
						_site = null
						_house_done = true)
				_wait = 1.5
				return "busy"
	return "no"


func _planned() -> Dictionary:
	return game.plans.cells


## Builds the ghost cells within reach one after another while the bag has blocks.
func _run_build(delta: float) -> void:
	if not _go(_job.at, BY_GROUND * CELL, _job.cell, delta):
		return
	if not _planned().has(_job.cell) or _has(_job.item) == 0:
		_done(0.1)
		return
	_face(_job.at)
	if not _able("place") or game.controls.cooldown > 0.0:
		return
	if _ghosts().size() < _job.left:
		_job.left = _ghosts().size()
		_vain = 0
	else:
		_vain += 1
	if _vain > VAIN:
		_give_up("it is not built")
		return
	game.controls.build_step()
	game.controls.cooldown = maxf(game.controls.cooldown, 0.4)
